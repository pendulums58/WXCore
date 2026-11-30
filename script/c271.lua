-- PR-429 サード・ディスティニー
-- 以下の３つから１つを選ぶ。あなたのライフクロスが２枚以下の場合、代わりに２つまで選ぶ。
-- ①あなたのデッキの上からカードを３枚公開する。その中から好きな枚数の無色ではないシグニを場に出し、残りをトラッシュに置く。それらのシグニの【出】能力は発動しない。
-- ②対戦相手のトラッシュにあるカードを３枚まで対象とし、それらをゲームから除外する。
-- ③あなたのトラッシュからカードを３枚まで対象とし、それらをデッキに加えてシャッフルする。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local most=Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()<=2 and 2 or 1
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,most,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  -- 사용 코스트로 낸 에나도 ③의 대상(FAQ 2)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetLabel()
    if m&2~=0 then Duel.SelectTarget(tp,nil,tp,0,LOCATION_TRASH,0,3,nil) end
    if m&4~=0 then Duel.SelectTarget(tp,nil,tp,LOCATION_TRASH,0,0,3,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    -- 순서는 ①②③(FAQ 1)
    if m&1~=0 then
      local g=Duel.GetDecktopGroup(tp,3)
      if g:GetCount()>0 then
        Duel.RevealCards(g)
        -- 동시에 장에 낸다: 함께 낼 수 있는 조합만(FAQ 3)
        local cand=g:Filter(function(x) return x:IsSigni() and x:GetColor()~=0 end,nil)
        Duel.SetSelectCheck(function(sg) return sg:GetCount()==0 or Duel.CanPutAll(sg,tp) end)
        for x in Duel.SelectCards(tp,cand,0,3):Iter() do Duel.PutOnField(x,tp,true) end
        local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
        if rest:GetCount()>0 then Duel.SendToTrash(rest,REASON_EFFECT) end
      end
    end
    local tg=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if m&2~=0 then
      local g=tg:Filter(function(x) return x:GetControler()~=tp end,nil)
      if g:GetCount()>0 then Duel.Exclude(g) end
    end
    if m&4~=0 then
      Duel.SendToDeckShuffle(tg:Filter(function(x) return x:GetControler()==tp end,nil),tp)
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(e1)
end
