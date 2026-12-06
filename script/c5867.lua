-- WXDi-P15-002 パワーオブストラグル
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- このピースを使用する際、使用コストとして追加でエクシード４を支払ってもよい。
-- 以下の４つから２つまで選ぶ。追加でエクシード４を支払っていた場合、代わりに３つまで選ぶ。
-- ①あなたのトラッシュから＜闘争派＞のシグニを２枚まで対象とし、それらを場に出す。
-- ②あなたの＜闘争派＞のシグニ１体を選び、ターン終了時まで、それは【Ｓランサー】を得る。
-- ③対戦相手のデッキの上からカードを１０枚トラッシュに置く。
-- ④次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋10000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 추가 엑시드 4는 사용할 때 정한다(모드 수가 바뀐다). 같은 것은 두 번 고를 수 없다(FAQ 4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetDeclare(function(e,tp)
    local n=0
    for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do n=n+l:GetUnderGroup():GetCount() end
    local ex=n>=4 and Duel.SelectYesNo(tp,e:GetHandler(),aux.Stringid(id,4))
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,ex and 3 or 2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))) do m=m|(1<<i) end
    e:SetLabel(m|(ex and 16 or 0))
  end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()&16==0 then return end
    local g=Group.CreateGroup()
    for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do g:Merge(l:GetUnderGroup()) end
    Duel.SendToLrigTrash(Duel.SelectCards(tp,g,4,4),REASON_COST+REASON_EXCEED)
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    local f=aux.ClassFilter(SYS_TOUSOUHA,0)
    if m&1~=0 then
      Duel.SetSelectCheck(function(g) return Duel.CanPutAll(g,tp) end)
      for x in Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,0,2,nil):Iter() do
        if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
      end
    end
    -- ①로 낸 시그니도 고를 수 있다(처리할 때 고른다, FAQ 2)
    if m&2~=0 then
      local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(f,tp,LOCATION_SIGNI,0,nil),1,1):GetFirst()
      if x then aux.GrantKeyword(e,x,EFFECT_S_LANCER) end  -- [まで] ターン終了時まで
    end
    if m&4~=0 then
      local g=Duel.GetDecktopGroup(1-tp,10)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end
    -- 그때 장에 있는 시그니만(FAQ 3)
    if m&8~=0 then
      for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
        -- [まで] 다음 상대 턴 종료 시까지
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_UPDATE_POWER)
        e1:SetValue(10000)
        e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
        x:GrantEffect(e1)
      end
    end
  end)
  c:RegisterEffect(e1)
end
