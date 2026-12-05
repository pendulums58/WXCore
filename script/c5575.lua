-- WXDi-P11-003 トリックスター・スターダム！ (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- このゲームの間、あなたは以下の能力を得る。
-- 『【自】：あなたのメインフェイズ開始時、以下の３つからまだ選んでいないもの１つを選ぶ。
-- ①カードを２枚引く。
-- ②【エナチャージ２】
-- ③あなたのトラッシュからシグニ１枚を対象とし、それをデッキの一番上に置く。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】. 다 고른 뒤에는 아무것도 없다(FAQ 1)
    local used={}
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_PHASE_START+PHASE_MAIN)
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
      if k==0 then
        Duel.Draw(p,2)
      elseif k==1 then
        Duel.EnaCharge(p,2)
      else
        local tc=Duel.SelectTarget(p,Card.IsSigni,p,LOCATION_TRASH,0,1,1,nil):GetFirst()
        if tc then Duel.SendToDeckPosition(tc,1) end
      end
    end)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
end
