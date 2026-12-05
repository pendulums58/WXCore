-- WXDi-P11-002 ミステリアス・チョイス (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- このゲームの間、対戦相手は以下の能力を得る。
-- 『【自】：あなたのターン終了時、以下の３つからまだ選んでいないもの１つを選ぶ。
-- ①あなたは手札を２枚捨てる。
-- ②あなたのエナゾーンからカード２枚を選びトラッシュに置く。
-- ③あなたは自分のシグニ１体を選びトラッシュに置く。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」 상대 플레이어가 얻는 【自】. 고르는 것은 상대(FAQ 1), 다 고른 뒤에는 아무것도 없다(FAQ 3)
    local used={}
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_TURN_END)
    g:SetCondition(function(e2,p) return Duel.GetTurnPlayer()==p and not (used[0] and used[1] and used[2]) end)
    g:SetOperation(function(e2,p)
      local map,opts={},{}
      for i=0,2 do
        if not used[i] then
          map[#map+1]=i
          opts[#opts+1]=aux.Stringid(id,i)
        end
      end
      local k=map[Duel.SelectOption(p,table.unpack(opts))+1]
      used[k]=true
      -- 없으면 아무 일도 없지만 고른 것으로 친다(FAQ 2)
      if k==0 then
        aux.Discard(p,2)
      elseif k==1 then
        local en=Duel.GetMatchingGroup(nil,p,LOCATION_ENA,0,nil)
        if en:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(p,en,math.min(2,en:GetCount()),2),REASON_EFFECT) end
      else
        local sg=Duel.GetMatchingGroup(Card.IsSigni,p,LOCATION_SZONE,0,nil)
        if sg:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(p,sg,1,1),REASON_EFFECT) end
      end
    end)
    g:SetOwnerPlayer(1-tp)
    Duel.RegisterEffect(g,1-tp)
  end)
  c:RegisterEffect(e1)
end
